"""Literal ElderRunestone2 HUD geometry and backward-compatible rich tooltip API."""
import unittest
from xml.etree import ElementTree

from ..core.compiler import Compiler
from ..core.design_rules import layers_at
from ..core.registry import Registry
from ..renderer.svg import FontBook, SVG


class BatchBHUDTests(unittest.TestCase):
    def setUp(self):
        self.compiler = Compiler(Registry())

    def layers(self, name, **params):
        return [layer for _, layer in layers_at(self.compiler.compile(name, params=params)['layers'])]

    def test_wave_subtitle_tracks_measured_localized_title(self):
        for title in ['Wave 12', 'Dalga 125']:
            layers = self.layers('component.plaque.wave', title=title)
            text = [layer for layer in layers if layer.get('type') == 'text']
            self.assertEqual(text[0]['typography']['fontSize'], 30)
            self.assertEqual(text[1]['typography']['fontWeight'], 800)
            self.assertEqual(text[1]['x'], 36 + self.compiler.text_width(title, text[0]['typography']))

    def test_resource_wells_and_values_follow_reference(self):
        layers = self.layers('component.plaque.resource', mana='42', stones='73')
        wells = [layer for layer in layers if layer.get('type') == 'rect' and layer.get('w') == 176]
        self.assertEqual([(well['x'], well['y'], well['h']) for well in wells], [(10, 10, 40), (194, 10, 40)])
        counters = [layer for layer in layers if layer.get('type') == 'text']
        self.assertEqual([(text['text'], text['x'], text['y']) for text in counters], [('42', 56, 38), ('73', 240, 38)])

    def test_start_wave_gold_and_existing_reference_buttons(self):
        gold = self.layers('component.button.start_wave')
        diamonds = [layer for layer in gold if layer.get('type') == 'regular_polygon']
        self.assertEqual([(layer['cx'], layer['cy'], layer['r']) for layer in diamonds], [(14, 22, 4), (206, 22, 4)])
        for danger in (False, True):
            layers = self.compiler.compile('decoration.button.reference', params={'danger': danger})['layers']
            self.assertEqual(len(layers), 4)
            self.assertFalse(any(layer.get('type') == 'regular_polygon' for layer in layers))
        composition = self.compiler.compile('component.plaque.wave_start')
        self.assertEqual(composition['size']['h'], 124)
        self.assertEqual(composition['layers'][1]['transform']['translate'], [110, 80])

    def test_rich_tooltip_keeps_original_runs_api(self):
        params = {'title': 'Ice G2', 'runs1': [{'text': 'Chills', 'underline': True, 'weight': 800}], 'runs2': [{'text': '2 s'}]}
        rich = self.compiler.compile('component.tooltip.rich', params=params)
        old = self.compiler.compile('component.tooltip.obsidian', params=params)
        rich_layers = list(layers_at(rich['layers']))
        texts = [layer for _, layer in rich_layers if layer.get('type') == 'text']
        self.assertEqual([layer['text'] for layer in texts[:1]], ['Ice G2'])
        self.assertEqual(texts[1]['runs'], params['runs1'])
        self.assertEqual(rich['size'], old['size'])

    def test_measured_runs_preserve_segment_spaces_without_changing_legacy(self):
        fonts = FontBook()
        fonts.refresh()
        rich = self.compiler.compile('component.tooltip.rich')
        root = ElementTree.fromstring(SVG(fonts).compile(rich))
        spans = list(root.iter('{http://www.w3.org/2000/svg}tspan'))
        x = 22
        for span in spans[:4]:
            self.assertAlmostEqual(float(span.attrib['x']), x, places=2)
            x += fonts.measure(span.text, {
                'fontFamily': 'Nunito', 'fontSize': 17,
                'fontWeight': int(span.attrib.get('font-weight', 600)),
                'lineHeight': 1.45, 'letterSpacing': 0,
            })
        old = self.compiler.compile('component.tooltip.obsidian')
        root = ElementTree.fromstring(SVG(fonts).compile(old))
        self.assertTrue(all('x' not in span.attrib for span in root.iter('{http://www.w3.org/2000/svg}tspan')))
