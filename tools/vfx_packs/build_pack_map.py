"""Generate the reviewable runtime recipe map; declarations are not GPU visibility evidence.

Round 9: counts area_surface and flow textures alongside pack/flip layers (61/61 disk),
renders Kule (tower) and Cagri (summon) element columns, and documents the R9
chain/beam body spines (bb_zap_lightning_01 + bolt flow / bb_base_beam beam_length).
Round 10 (REVIEW_9 / GLM-9): documents the R10 matrix closure (per-element impact/burst
probe), the dead empty family keys' removal, the conscious focus/punch/golem_hurt
exceptions, and the camp_cleared 'hot' reward exception.
"""
import json
from pathlib import Path
import runpy

ROOT = Path(__file__).resolve().parents[2]


def assets(value):
    packs, flips = set(), set()
    if isinstance(value, dict):
        if value.get('layer') == 'pack':
            packs.add(value['fx'])
        if value.get('layer') == 'flip' or ('tex' in value and 'layer' not in value):
            flips.add(value['tex'])
        # GLM r8-1: area_surface textures (bb_fire_area, bb_dark_area) are real drawn
        # pack spines; dropping them hid R8's own area work from the map.
        if value.get('layer') == 'area_surface':
            flips.add(value['tex'])
        # R9: flow layers (the chain bolt card) are drawn textures too.
        if value.get('layer') == 'flow':
            flips.add(value['tex'])
        for child in value.values():
            p, f = assets(child)
            packs |= p
            flips |= f
    elif isinstance(value, list):
        for child in value:
            p, f = assets(child)
            packs |= p
            flips |= f
    return packs, flips


def describe(value):
    p, f = assets(value)
    return ', '.join(sorted(p | f)) or '—'


def main():
    data = json.loads((ROOT / 'data/vfx_styles_v1.json').read_text())
    packs, flips = assets(data)
    # R10 (REVIEW_9-1): the beam/chain BODY spines (elements.X.beam.fx, elements.X.chain.body.fx)
    # are runtime-called pack scenes consumed by vfx._beam_body / _chain_body, not kit.play
    # layers; count them so the map reflects every Binbun scene actually played (47/47).
    for element in data['elements'].values():
        beam = element.get('beam', {})
        if isinstance(beam, dict) and beam.get('fx'):
            packs.add(beam['fx'])
        body = element.get('chain', {}).get('body', {})
        if isinstance(body, dict) and body.get('fx'):
            packs.add(body['fx'])
    # Status loop topology and death causes follow the carried element (runtime note
    # per GLM r7-3); the authored fallback mapping lives in status_recipes.py.
    status_defs = runpy.run_path(str(ROOT / 'tools/vfx_packs/status_recipes.py'))['DEFINITIONS']
    status_by_element = {}
    for status, (tex, first, last, el, native) in status_defs.items():
        status_by_element.setdefault(el, []).append('%s(%s)' % (status, tex))
    stun = data['statuses'].get('stun', {})
    if stun.get('loop', {}).get('cards'):
        status_by_element.setdefault(stun.get('element', 'light'), []).append('stun(%s)' % stun['loop']['cards'][0]['tex'])
    death_cause = {'fire': 'ash', 'poison': 'melt', 'ice': 'shatter', 'electric': 'spark',
                   'blood': 'blood', 'arcane': 'crystal'}
    # Kule (tower) and çağrı (summon) families are event-level compositions painted by the
    # tower/rune element (GLM r8-3): the same scene set serves every element row.
    tower_pack = assets(data['events'].get('cast_ring', []))[0] | assets(data['events'].get('charge', []))[0]
    tower_flip = assets(data['events'].get('cast_ring', []))[1] | assets(data['events'].get('trap_set', []))[1] \
        | assets(data['events'].get('trap_fire', []))[1]
    summon_pack = assets(data['events'].get('summon', []))[0] | assets(data['events'].get('unsummon', []))[0]
    summon_flip = assets(data['events'].get('summon', []))[1] | assets(data['events'].get('unsummon', []))[1]
    tower_cell = ', '.join(sorted(tower_pack | tower_flip)) or '—'
    summon_cell = ', '.join(sorted(summon_pack | summon_flip)) or '—'
    rows = ['# VFX paket eşlemesi — tur 12', '',
            'Uygulama adayıdır. Bu tablo runtime tariflerini okur; görüntüde görünme ve kalite kanıtı değildir.',
            'Hedef ≥30 farklı Binbun sahnesi ve ≥45 flipbook. Sayım testi açık pack/flip katmanlarını sayar;',
            'bu harita ayrıca alan yüzey dokularını (area_surface) ve durum döngü kartlarını da kapsar. GPU kanıtı',
            'Claude çekimi ve bağımsız eleştirmen kapısıdır.', '',
            '## Element × aile', '',
            'Durum ve ölüm renkleri runtime bağlamından taşınır (vuruşun taşıdığı element gövdeyi boyar);',
            'durum sütunu yazarılan doku/siluet eşlemesidir, ölüm sütunu o elementin neden seçtiği geçiş türüdür.',
            'Kule/çağrı aileleri olay tarifesidir ve kule/rün elementiyle boyanır (her satır aynı sahne setini oynar).', '',
            '| Element | Vuruş | Burst | Alan | Mermi | Kule | Çağrı | Durum | Ölüm |',
            '|---|---|---|---|---|---|---|---|---|']
    for el, element in data['elements'].items():
        family = data['families']['element_flip'].get(el, {})
        rows.append('| ' + ' | '.join([el, describe(element.get('impact', [])),
                    describe(family.get('burst', [])), describe(element.get('area', [])),
                    describe(family.get('head', [])),
                    tower_cell, summon_cell,
                    ', '.join(status_by_element.get(el, ['taşınan element'])) or 'taşınan element',
                    death_cause.get(el, 'poof (bağlam)')]) + ' |')
    rows += ['', '## Zincir / ışın gövde ve temas eşlemesi', '',
             'R9: zincir GÖVDESİ bb_zap_lightning_01 sahnede (6 birimlik silindir hop üzerine ölçeklenir,', '',
             'taban sıçrama parçaları ZapImpact/ZapSphere/ZapGlow gizli) ve atlas bolt kartı a→b akar;', '',
             'ışın GÖVDESİ bb_base_beam sahnede beam_length özelliğiyle kaynaktan hedefe gerilir', '',
             '(vfx._beam_body / vfx._chain_body). R10 (REVIEW_9-1): yerel beam_length kökün kalınlık', '',
             'ölçeğine bölünür, böylece native uç her ramp/uzunlukta TAM hedefe oturur (test dünyada ölçer);', '',
             'ışın delme teması (link_impact) artık kesik + kısa flaştır — yönsüz ışın silindiri yok.', '',
             'Ribbon yalnız çekirdek çizgiyi ve yönü tutar; temas tarifleri (link_impact) element başına aşağıdadır.', '',
             '| Element | Gövde | Bağ teması (link_impact) |', '|---|---|---|']
    for el in data['elements']:
        body = 'ışın: bb_base_beam (beam_length)' if el == 'light' else 'zincir: bb_zap_lightning_01 + bolt akışı'
        rows.append('| ' + el + ' | ' + body + ' | ' + describe(data['families']['element_flip'].get(el, {}).get(
            'link_impact', data['families'].get('link_impact', []))) + ' |')
    rows += ['', '## Durum / ölüm / olay aileleri', '',
             'Element bu tariflerde runtime bağlamından taşınır; durum adı rengi zorlamaz.', '',
             '| Runtime yolu | Binbun / flipbook |', '|---|---|']
    for category in ['statuses', 'deaths', 'events']:
        for key, value in data[category].items():
            rows.append(f'| `{category}.{key}` | {describe(value)} |')
    rows += ['', '## Ölçek ve düzenleme sözleşmesi', '',
             '- Yeni vuruş: Binbun doğal hareketi + anime yıldızı + element kesiti + aşınan artık; hedef birimi 0,72, tavan 0,9 dünya yarıçapı.',
             '- Burst: doğal Binbun kompozisyonu 1,25 yarıçap; paket silueti, erken yıldız ve geç element artığı. Dünya kartının tüm köşegeni 1,8 sınırında.',
             '- Paketler body/mid/body doygun renklerle oynar. Hide/params sahneye özeldir: ateş burst dolgusu ImpactSphere/MeshInstance3D3, kül Core, ışık temas Particles çıkarılır; kaynak sahneler korunur.',
             '- Kalkan kırılması yeni küre kurmaz; eski kabuk havuza döner, kısa shatter ve ayrılan kıvılcımlar aura sınırında söner.',
             '- Alanlar gerçek mekanik R içindedir. Kalıcı rota UV.x rota teğetidir: akım geriye taşır, girdap gerçek anchor çevresinde iki yandan toplar.',
             '- R9: mermi başları element başına farklı native sahne (basic/javelin/wave ailesi + evil/fire projectile), hepsi >=0,25 dünya yarıçapı; lava_blob ve mermi bağları aynı tabanı ölçülür (vfx_size_probe).',
             '- R9: zincir/ışın GÖVDESİ paket omurgalı (bb_zap_lightning_01 + bolt akışı / bb_base_beam + beam_length); ribbon çekirdek çizgiyi tutar. R10: ışın ucu dünyada tam hedefe oturur, alan içleri (akım/girdap) paket kartlarıyla sürekli eylemli, tam matris (impact/burst per element) ölçülüdür.',
             '- R10 (REVIEW_9-4): rün tak/çıkar hava beatleri GERÇEK soket yüksekliğine bağlanır (current/prism G1 = 0,864/1,9008 dünya; socket_y = tower.orbit.position.y); zemin sigili zeminde kalır, çıkarma halkası soketten yukarı AYRILIR (rise).',
             '- R10 (REVIEW_9-5): çağrı portali zeminde açılır (bb_portal ground halkası + yan kesitler), modeli örtmez; golem çekimi unsummon penceresinin (1,60-2,05 s) İÇİNDE kare taşır ve doğrulayıcı bunu şart koşar.',
             '- R8 durum/ölüm adayı aşağıda gerçek tetik, ömür ve bütün kart/pack ayarlarıyla gösterilir. R10 durum silüetleri (blind baş üstü AÇIK çapraz, burn gövdeyi örtmeyen yükselen diller + alçak titreme, stun ayrı dönen hit_star yıldızları, imprint okunur rune taç sigili, poison sarma+damla tek birim) aynı 1,5-2,5 H zarfındadır.', '',
             '## Mevcut kullanım ve eksikler', '',
             f'- Tarif ağacında {len(packs)} farklı Binbun kimliği (ışın/zincir GÖVDE sahneri dâhil); doku referansları (durum döngüleri dahil) {len(flips)}.',
             '- Kesin katman sayımı: `bash tests/run.sh -- --only vfx_pack_usage`; eksikler testte başarısızdır, kayıtlı paket sayısı kullanılmış sayılmaz.',
             '- Bütün element/family burst ve contact örnekleri katalogdadır. Steam, cast_ring, fire_field, ash, ash_crown ve crater için ayrı runtime girişleri eklendi.',
             '- R10 matris kapanışı (REVIEW_9-9 / GLM-9-1): vfx_size_probe artık 13 elementin HER birinin impact ve burst girişini ölçer (impact_<el>, burst_<el>), tick_fire/poison/blood ve support_heal dâhil; test_vfx_sizes otomatik sınar.',
             '- R10 (GLM-9-3): boş families.hit/area anahtarları ve "*" yedek satırı kaldırıldı; Vuruş/Alan sütunu doğrudan elements.X.impact ve elements.X.area üzerinden gelir. Unutulan bir element satırı artık sessizce hiçbir şey çizmez, testte düşer.',
             '- Bilinçli istisnalar: focus nişangâhı prosedürel hedefleme UI ipucudur, VFX paket sözleşmesi dışıdır (GLM-9-4 kararı); punch (0,467) ve golem_hurt (0,399) küçük vuruş ipuçlarıdır — tabansız, bilinçli (GLM-9-6).',
             '- Bilinçli istisna: events.camp_cleared bb_hit_02 primary=hot (poison bağlamı #F4FFB8 sol yeşil-beyaz) — görevin "yeşil/beyaz ödül anı" tercihi (enemy_camps.gd:143), beyaz yıkama değil (GLM-9-5).',
             '- Bilinçli taban kararları (GLM-10-2): tick = durumla bağlı KÜÇÜK aksandır; asıl okumayı gövde skin nabzı + üstteki glif pop\'u taşır (TASK Ek-17:10), ölçülü değerler tick_fire/tick_poison 0,576, tick_blood 0,5184 — tabansız, bilinçli. support_heal = müttefik üzerinde tek net onarım işareti (R11: 0,42 tarif yıldızı + yükselen kıvılcım sütunu; ölçülen zarf 0,3024), tabansız, bilinçli.',
             '- Katalog eşliği tek başına tüm shipped girişlerin tetik/ömür kabulü değildir; tam runtime kapsam matrisi ve bütün karelerin bağımsız görsel kabulü açıktır.', '']
    rows += ['', '## R8 durum: gerçek tetik ve ömür fixture matrisi', '',
             '`tests/test_vfx_round8.gd` altı gerçek modelde bütün aktif durumları .30/1.20/1.39 saniyede korur, ardından e.st silinince loop/kart/native havuz dönüşünü sınar. GPU: status/<ad>, close=8 / game=24, .05/.20/.50/.80/1.30/1.70 s; left=1.4 s, son kare gerçek bitiştir.', '',
             '| Durum | Native sahne / ayarlar | Gövde + baş üstü kart ayarları | Element |',
             '|---|---|---|---|']
    for status, value in data['statuses'].items():
        loop = value.get('loop', {})
        if not loop.get('cards'): continue
        cards = loop['cards']
        native = loop.get('pack', {})
        rows.append('| ' + status + ' | `' + json.dumps(native, ensure_ascii=False) + '` | `' + json.dumps(cards, ensure_ascii=False) + '` | ' + value.get('element', 'runtime') + ' |')
    rows += ['', 'Kart center/height/width/spread değerleri gerçek model yüksekliğinin oranıdır; toplam zarf 1,5-2,5 H sözleşmesi test_vfx_round8 ile ölçülür (R9: burn .18-2.06, blind .25-2.05, poison .15-2.03, stun 0-2.10, imprint .04-2.05 H). Ground kartı baş üstü siluetiyle birlikte ölçülür. Native radius_height aynı gerçek H ile çarpılır. first/last/crop dolu atlas aralığı ve saydam kenar penceresidir; loop_phase bağımsızdır; take() havuz kartını varsayılan pencereye döndürür (REVIEW_8-1). Modeller boyanmaz.', '',
             '## R8 ölüm: erken eylem → geç artık', '',
             'Gerçek giriş `vfx.death(e)`; vitrin death/<neden> yanma/donma/zehir/kan/şarj/mana_mark durumunu kurar. Model gerçek ölümdeki gibi kaldırılır. .017/.06/.22/.40/.65/1.10 s; `tests/test_vfx_sizes.gd` gerçek neden ve >=0.8 yarıçapı doğrular.', '',
             '| Neden | Katmanlar (sahne/atlas, ölçek, renk, hide/params, gecikme/ömür) |', '|---|---|']
    for cause, layers in data['deaths'].items():
        rows.append('| ' + cause + ' | `' + json.dumps(layers, ensure_ascii=False) + '` |')
    rows += ['', 'Renk: durum element/carried bağlamının body/mid tonları; kül/duman `tone=smoke` ile aynı paletin smoke/dark tonlarına dönüşür. ash .20 s yanmadan sonra collapse + .22 s gecikmeli İNCE duman (n=2, alpha .5, ayrık saatler) + .28 s yönlü kül + .34 s zemin artığı — koyu kart yığını değil (REVIEW_8-3); shatter ayrılan parçalara, melt yere yayılan halkaya dönüşür.', '',
             '## Saat ve teslim kapıları', '',
             'Native AnimationPlayer manual advance(dt), GPUParticles speed_scale ve kopyalanmış shader pack_time aynı kit/simülasyon saatindedir. 1×/3×/pause/resume/havuz reuse `tests/test_vfx_round8.gd` ile sınanır; GPU parçacık zaman çizgisi için host çekimi hâlâ gereklidir.',
             'Gerçek motor argüman sınırı `tests/python/test_vfx_cli_selection.py` ile legacy --only ve --group için doğrulanır. Eski kirli indeksler yeni GPU kanıtı sayılmaz.', '']
    (ROOT / 'docs/design/vfx_pack_map.md').write_text('\n'.join(rows))
    print(f'pack map: {len(packs)} Binbun, {len(flips)} texture references including loops')


if __name__ == '__main__':
    main()
