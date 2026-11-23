"""Status loops: active atlas windows, body wrap and a distinct overhead silhouette.
UV cropping removes transparent atlas padding; source pixels remain untouched.
Round 10 (REVIEW_9-2): blind = an OPEN crossed pair at the head (no golden blob),
stun = separate rotating hit_star cards circling the head, imprint = one readable
rune sigil crown, burn = narrow upward tongues that never cover the body, poison =
a tight wrap whose drip crown sits on the wrap (one readable unit). Every envelope
keeps the measured 1.5..2.5 model-height contract.
"""
import json
from pathlib import Path
from PIL import Image
ROOT = Path(__file__).resolve().parents[2]
BOOKS = json.loads((ROOT / 'data/vfx_flipbooks_v1.json').read_text())['books']


def card(tex, first, last, center, height, width, n=1, spread=0., **kw):
    meta = BOOKS[tex]
    image = Image.open(ROOT / 'assets/vfx/flipbooks' / (tex + '.png')).getchannel('A')
    gx, gy = meta['grid']; w, h = image.width // gx, image.height // gy
    boxes = []
    for i in range(first, last + 1):
        frame = image.crop((i % gx * w, i // gx * h, (i % gx + 1) * w, (i // gx + 1) * h))
        box = frame.point(lambda a: 255 if a > 107 else 0).getbbox()
        if box: boxes.append(box)
    assert len(boxes) == last - first + 1, tex + ': empty active frame'
    x0 = max(0, min(b[0] for b in boxes) - 2); y0 = max(0, min(b[1] for b in boxes) - 2)
    x1 = min(w, max(b[2] for b in boxes) + 2); y1 = min(h, max(b[3] for b in boxes) + 2)
    return dict(layer='flip', tex=tex, first=first, last=last, center=center,
                height=height, width=width, n=n, spread=spread,
                crop=[x0/w, y0/h, (x1-x0)/w, (y1-y0)/h], **kw)


# Heights are fractions of the actual approved model height, never body radius.
# (tex, first, last, authored fallback element, native scene) — the runtime always
# repaints through the carried element; this mapping feeds docs/vfx_pack_map.md.
DEFINITIONS = {
    'burn': ('flames', 2, 6, 'fire', 'bb_basic_fire_01'),
    'poison': ('splash_up', 3, 6, 'poison', 'bb_ball_evil_01'),
    'bleed': ('drops', 0, 2, 'blood', None),
    'charge': ('elec_bolt', 0, 15, 'electric', 'bb_ball_lightning_01'),
    'cold': ('bb_shatter', 0, 6, 'ice', None),
    'slow': ('bb_swing', 0, 1, 'ice', None),
    'wet': ('drops', 0, 2, 'water', None),
    'lit': ('hit_arrow', 1, 4, 'light', None),
    'blind': ('smoke', 2, 6, 'light', None),
    'shred': ('bb_claw', 1, 2, 'physical', None),
    'mana_mark': ('rune_ring', 0, 0, 'arcane', 'bb_blank_charge'),
    'imprint': ('rune_ring', 0, 0, 'arcane', None),
    'prime': ('hit_arrow', 1, 4, 'arcane', None),
    'trailing': ('bb_swing', 0, 1, 'fire', None),
    'support_buff': ('rune_ring', 0, 0, 'arcane', None),
    'haste': ('hit_arrow', 1, 4, 'arcane', None),
}


def recipes():
    definitions = DEFINITIONS
    # Stun (R11 / REVIEW_10-1): the head cards ORBIT — the root turns around the enemy's
    # axis (monitor `_flip_loop` "orbit"), so the three hit_star daze stars genuinely
    # circle the head; a gold crown star keeps the 1.5-2.5 H envelope without wrapping
    # the body.
    stun_head = card('hit_star', 0, 5, 1.3, .45, .45, n=3, spread=.3)
    stun_crown = card('bb_hit_a', 2, 6, 1.9, .4, .5, n=1, spread=0., roll=.5)
    stun_low = card('hit_star', 0, 5, .35, .5, .45, n=1, spread=0.)
    result = {'frozen': {}, 'stun': {'element': 'light',
                                     'loop': dict(cards=[stun_head, stun_crown, stun_low], fps=10., tone='duo', blend='mix', orbit=2.2)}}
    for status, (tex, first, last, el, native) in definitions.items():
        # Body wrap + a distinct overhead silhouette. R11 (REVIEW_10-1, Claude r10 art
        # direction): the shared body SKIN now carries the status pattern, so the pack
        # loop shrinks to compact rising silhouettes around the body (1-1.5x body, never a
        # flat blob or a path-filling cloud) while the crowns keep the measured
        # 1.5..2.5 model-height envelope (test_vfx_round8/round9 assert it):
        #   burn   -> three narrow flame tongues climbing the chest, no dust plate at the
        #             feet (the skin chars them), the crown flame stays;
        #   blind  -> one OPEN crossed pair at the head, enlarged so the X resolves at the
        #             opening zoom, plus a thin low haze;
        #   poison -> a tight rising bubble column with the drip crown sitting on it;
        #   imprint -> the crown is the readable rune sigil over the ground circle.
        if status == 'burn':
            # Three narrow tongues climb from the shins (the span keeps the 1.5..2.5 H
            # contract); no dust plate at the feet — the skin chars them instead. R12
            # (REVIEW_11-1): spread widened so the three tongues read as DISCRETE flames,
            # not one wide orange smear around the chest.
            cards = [card(tex, first, last, .9, .85, .22, n=3, spread=.34),
                     card(tex, first, last, 1.9, .35, .4, n=1, spread=0.)]
        elif status == 'blind':
            cards = [card('bb_slash', 2, 8, 1.55, .72, .68, n=1, spread=0., roll=.785),
                     card('bb_slash', 2, 8, 1.55, .72, .68, n=1, spread=0., roll=-.785),
                     card('dust', 2, 6, .35, .38, .55, n=1, spread=0.)]
        elif status == 'poison':
            # R12 (REVIEW_11-1): the native bb_ball_evil_01 keeps ONLY its rising particle
            # layer — the vendor Aura quad (2.4x2.4 glow sheet) and the displaced Ball
            # sphere were the solid green cut sections that swallowed the enemy and the
            # lane in the r11 game frames. Two sparse splash cards carry the bubbles.
            cards = [card(tex, first, last, .7, 1.0, .3, n=2, spread=.3),
                     card('drops', 0, 2, 1.6, .4, .45, n=2, spread=0., roll=.4)]
        elif status == 'imprint':
            cards = [card('magic_circle', 0, 0, .04, 1.2, 1.2, ground=True),
                     card('rune_ring', 0, 0, 1.7, .6, .6)]
        else:
            wrap = card(tex, first, last, .85, 1.5, .85, n=3, spread=.22)
            crown = card(tex, first, last, 1.8, .48, .62, n=1, spread=0.)
            if status in {'wet', 'bleed'}:
                wrap.update(width=.5, n=3, spread=.32)
            if status in {'slow', 'mana_mark', 'support_buff'}:
                wrap.update(ground=True, center=.04, width=1.2, height=1.2, n=1, spread=0.)
            cards = [wrap, crown]
        loop = dict(cards=cards, fps=10., tone='duo', blend='mix')
        if native:
            # R11: the native pack stays a SMALL rising particle layer (the skin owns the
            # body). R12 (REVIEW_11-1): bb_ball_evil_01 hides its filled cut surfaces too —
            # Core (solid core ball), Aura (the 2.4x2.4 glow sheet) and Ball (the displaced
            # sphere) all render on no layer; only the sparse bubble particles remain, so
            # poison can no longer paint a full-width slab over the enemy.
            hide = ['Core', 'Glow'] if status == 'burn' else ['Core', 'Glow', 'Aura', 'Ball']
            loop['pack'] = dict(layer='pack', fx=native, radius_height=.26 if status == 'burn' else .22,
                                hide=hide,
                                params={'emission':1., 'edge_hardness':1., 'flame_density':.25,
                                        'proximity_fade':False})
        result[status] = {'loop':loop}
    return result
