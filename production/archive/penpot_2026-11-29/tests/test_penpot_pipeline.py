"""Docker-free image, adapter, provenance and apply regression tests."""
from pathlib import Path
import importlib.util
import base64
import json
import shutil
import sys
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('penpot_pipeline', ROOT / 'tools/penpot_pipeline.py')
pp = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pp)
FIX = ROOT / 'tests/fixtures/penpot'
ART = ROOT / 'tests/artifacts/penpot_tests'
POLICY = json.loads(pp.POLICY.read_text())
ID1 = '00000000-0000-0000-0000-000000000001'
ID2 = '00000000-0000-0000-0000-000000000002'


class PipelineTests(unittest.TestCase):
    def setUp(self):
        ART.mkdir(parents=True, exist_ok=True)
        self.temp = tempfile.TemporaryDirectory(dir=ART)
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.source = self.root / 'tests/fixtures'
        self.source.mkdir(parents=True)
        self.dest = self.root / 'assets/ui'
        self.dest.mkdir(parents=True)
        self.stage = self.root / 'tests/artifacts/stage'
        self.out = self.root / 'tests/artifacts/audit'
        for name, data in json.loads((FIX / 'fixtures.json').read_text())['pngs'].items():
            (self.source / name).write_bytes(base64.b64decode(data))

    def codes(self, fixture, name=None, policy=None):
        path = self.source / (fixture + '.png')
        if name:
            renamed = self.source / (name + '.png')
            shutil.copyfile(path, renamed)
            path = renamed
        return {f['code'] for f in pp.audit_image(path, policy or {})['findings']}

    def fixture(self, entries=None):
        entries = entries if entries is not None else [
            {'name': 'rcui__gem15_common', 'media_id': ID1, 'created_at': '2026-01-01T00:00:00Z', 'path': 'bad_gem.png'},
            {'name': 'rcui__gem15_common', 'media_id': ID2, 'created_at': '2026-01-02T00:00:00Z', 'path': 'clean_gem.png'},
        ]
        path = self.source / 'media.json'
        path.write_text(json.dumps(entries))
        return pp.MediaAdapter(path, self.root)

    def pulled(self, fixture='clean_gem', name='gem15_common'):
        adapter = self.fixture([{'name': 'rcui__' + name, 'media_id': ID1,
                                 'created_at': '2026-01-01T00:00:00Z', 'path': fixture + '.png'}])
        return pp.pull(self.stage, adapter, root=self.root)

    def test_real_faulty_gem_is_exact_regression_source(self):
        record = json.loads((FIX / 'provenance.json').read_text())['bad_gem']
        self.assertEqual(pp.sha(self.source / 'bad_gem.png'), record['sha256'])
        self.assertEqual(record['source'], 'assets/ui/gem15_common.png')

    def test_clean_gem(self):
        self.assertEqual(self.codes('clean_gem', 'gem15_common', POLICY), set())

    def test_actual_bad_gem_detects_bracket_and_background(self):
        self.assertTrue({'edge_touch', 'opaque_background', 'corner_bracket'} <= self.codes('bad_gem'))

    def test_edge_touch(self):
        self.assertIn('edge_touch', self.codes('edge'))

    def test_transparent_is_empty(self):
        self.assertEqual(self.codes('empty'), {'empty'})

    def test_disconnected_edge_island(self):
        row = pp.audit_image(self.source / 'islands.png', {})
        island = next(f for f in row['findings'] if f['code'] == 'islands')
        self.assertEqual(island['edge_count'], 1)
        self.assertEqual(row['components'][1]['pixels'], 9)

    def test_alpha_analysis_uses_eight_neighbors(self):
        im = Image.new('L', (4, 4))
        for i in range(4): im.putpixel((i, i), 255)
        self.assertEqual(len(pp.components(im)), 1)

    def test_corner_bracket_even_when_not_opaque_rectangle(self):
        self.assertIn('corner_bracket', self.codes('bracket'))
        self.assertNotIn('opaque_background', self.codes('bracket'))

    def test_expected_2x_size(self):
        im = Image.new('RGBA', (16, 16));im.save(self.source / 'gem15_common.png')
        row = pp.audit_image(self.source / 'gem15_common.png', POLICY)
        self.assertIn('dimensions', [f['code'] for f in row['findings']])

    def test_odd_dimensions_detect_scale(self):
        Image.new('RGBA', (31, 32)).save(self.source / 'odd.png')
        self.assertIn('scale', self.codes('odd'))

    def test_nine_patch_clean(self):
        result = pp.nine_patch(pp.png(self.source / 'nine_clean.png'), [4] * 4)
        self.assertFalse(result.get('invalid'))
        self.assertTrue(all(s['mean_delta'] == 0 for s in result['seams']))

    def test_nine_patch_seam(self):
        policy = {'sprites': {'nine_seam': {'nine_patch': [4] * 4}}}
        self.assertIn('nine_patch_seam', self.codes('nine_seam', policy=policy))

    def test_nine_patch_margin_is_doubled(self):
        result = pp.nine_patch(pp.png(self.source / 'clean_gem.png'), [8] * 4)
        self.assertTrue(result['invalid'])
        self.assertEqual(result['pixel_margins'], [16] * 4)

    def test_family_size_and_alignment(self):
        self.stage.mkdir(parents=True)
        shutil.copyfile(self.source / 'clean_gem.png', self.stage / 'thing_common.png')
        im = pp.png(self.source / 'clean_gem.png')
        shifted = Image.new('RGBA', im.size);shifted.paste(im, (4, 0));shifted.save(self.stage / 'thing_rare.png')
        im.resize((40,40)).save(self.stage / 'thing_epic.png')
        report = pp.audit_directory(self.stage, {}, root=self.root)
        codes = [{f['code'] for f in r['findings']} for r in report['images']]
        self.assertTrue(all('family_size' in c for c in codes))
        self.assertEqual(sum('family_alignment' in c for c in codes), 2)

    def test_partial_stage_checks_installed_sibling(self):
        self.pulled()
        im = pp.png(self.source / 'clean_gem.png')
        shifted = Image.new('RGBA', im.size);shifted.paste(im,(4,0));shifted.save(self.dest / 'gem15_rare.png')
        report = pp.audit_directory(self.stage, POLICY, self.dest, self.root)
        self.assertIn('family_alignment', [f['code'] for f in report['images'][0]['findings']])

    def test_invalid_png_is_a_finding(self):
        (self.source / 'broken.png').write_text('not an image')
        self.assertEqual(self.codes('broken'), {'invalid_png'})

    def test_pull_latest_without_docker(self):
        with patch.object(pp.subprocess, 'run', side_effect=AssertionError('No subprocess')):
            report = pp.pull(self.stage, self.fixture(), root=self.root)
        self.assertEqual(report['records'][0]['media_id'], ID2)
        self.assertEqual(pp.sha(self.stage / 'gem15_common.png'), pp.sha(self.source / 'clean_gem.png'))
        self.assertEqual(list(self.dest.glob('*')), [])

    def test_pull_names_missing_fail_before_stage(self):
        with self.assertRaises(ValueError):
            pp.pull(self.stage, self.fixture(), ['missing'], root=self.root)
        self.assertFalse(self.stage.exists())

    def test_pull_manifest_alias(self):
        manifest = self.source / 'manifest.json';manifest.write_text(json.dumps({'alias': 'rcui__gem15_common'}))
        pp.pull(self.stage, self.fixture(), manifest=manifest, root=self.root)
        self.assertTrue((self.stage / 'alias.png').exists())

    def test_pull_rejects_nonempty_stage(self):
        self.pulled()
        with self.assertRaises(ValueError):
            pp.pull(self.stage, self.fixture(), root=self.root)

    def test_pull_rejects_runtime_destination(self):
        with self.assertRaises(ValueError):
            pp.pull(self.dest, self.fixture(), root=self.root)

    def test_pull_fixture_escape(self):
        adapter = self.fixture([{'name':'rcui__x','media_id':ID1,'created_at':'2026-01-01T00:00:00Z','path':'/etc/passwd'}])
        with self.assertRaises(ValueError):
            pp.pull(self.stage, adapter, root=self.root)
        self.assertFalse((self.stage / 'stage.json').exists())

    def test_reject_name_traversal(self):
        for name in ('../x', 'a/b', '', 'a;echo', 'a\n'):
            with self.subTest(name=name), self.assertRaises(ValueError): pp.valid_name(name)

    def test_adapter_sql_and_deterministic_latest(self):
        adapter = pp.MediaAdapter(root=self.root)
        rows = [{'name': "quote'file", 'media_id': ID1, 'created_at': '2026-01-01T00:00:00Z'}]
        with patch.object(adapter, 'command', return_value='\n'.join(json.dumps(r) for r in rows)) as call:
            self.assertIn("quote'file", adapter.rows({"quote'file"}))
        self.assertIn("'quote''file'", call.call_args.args[0][-1])
        self.assertIn('created_at desc, media_id desc', call.call_args.args[0][-1])

    def test_diff_new_changed_unchanged_missing(self):
        self.pulled()
        shutil.copyfile(self.source / 'bad_gem.png', self.dest / 'gem15_common.png')
        shutil.copyfile(self.source / 'clean_gem.png', self.stage / 'same.png')
        shutil.copyfile(self.source / 'clean_gem.png', self.dest / 'same.png')
        shutil.copyfile(self.source / 'clean_gem.png', self.stage / 'new.png')
        shutil.copyfile(self.source / 'clean_gem.png', self.dest / 'absent.png')
        result = pp.diff(self.stage, self.dest, self.out, self.root)
        self.assertEqual(result['summary'], {'new':1,'changed':1,'unchanged':1,'missing_in_stage':1})
        self.assertGreater(result['changed'][0]['changed_pixels'], 0)
        self.assertTrue((self.out / 'gem15_common.png').is_file())

    def test_diff_absence_only_from_complete_real_catalog_snapshot(self):
        report=self.pulled()
        shutil.copyfile(self.source/'clean_gem.png',self.dest/'absent.png')
        result=pp.diff(self.stage,self.dest,self.out,self.root)
        self.assertIsNone(result['missing_in_penpot'])
        report.update(source='docker',selection='all_rcui')
        pp.write_json(self.stage/'stage.json',report)
        result=pp.diff(self.stage,self.dest,self.out,self.root)
        self.assertEqual(result['missing_in_penpot'],['absent'])
        report['selection']='names';pp.write_json(self.stage/'stage.json',report)
        self.assertIsNone(pp.diff(self.stage,self.dest,self.out,self.root)['missing_in_penpot'])

    def test_diff_size_only_and_rgb_change_with_constant_alpha(self):
        self.stage.mkdir(parents=True)
        for p, size, color in [(self.stage/'resize.png',(34,32),'red'),(self.dest/'resize.png',(32,32),'red'),
                               (self.stage/'rgb.png',(32,32),'red'),(self.dest/'rgb.png',(32,32),'blue')]:
            Image.new('RGBA',size,color).save(p)
        result = pp.diff(self.stage,self.dest,self.out,self.root)
        self.assertEqual(len(result['changed']), 2)
        self.assertEqual(next(r for r in result['changed'] if r['name']=='rgb')['changed_pixels'],1024)

    def test_apply_clean_receipt_backup_and_import_report(self):
        self.pulled()
        shutil.copyfile(self.source / 'bad_gem.png', self.dest / 'gem15_common.png')
        old = pp.sha(self.dest / 'gem15_common.png')
        result = pp.apply(self.stage, POLICY, root=self.root)
        record = result['files'][0]
        self.assertEqual(result['status'],'applied')
        self.assertEqual(record['media_id'],ID1)
        self.assertEqual(record['previous_sha256'],old)
        self.assertEqual(pp.sha(self.root/record['backup']),old)
        self.assertEqual(pp.sha(self.dest/'gem15_common.png'),record['sha256'])
        self.assertEqual(record['import_settings']['status'],'missing')

    def test_apply_blocks_bad_gem(self):
        self.pulled('bad_gem')
        result = pp.apply(self.stage,POLICY,root=self.root)
        self.assertEqual(len(result['files']),0)
        self.assertEqual(len(result['skipped']),1)
        self.assertFalse((self.dest/'gem15_common.png').exists())

    def test_apply_named_allow_records_findings(self):
        self.pulled('bad_gem')
        result = pp.apply(self.stage,POLICY,['gem15_common'],self.root)
        self.assertTrue(result['files'][0]['allowed'])
        self.assertGreater(len(result['files'][0]['findings']),0)

    def test_apply_reaudits_and_does_not_trust_audit_json(self):
        self.pulled('bad_gem')
        (self.stage/'audit.json').write_text('{"summary":{"flagged":0}}')
        self.assertEqual(len(pp.apply(self.stage,POLICY,root=self.root)['skipped']),1)

    def test_apply_rejects_hash_change_even_with_allow(self):
        self.pulled()
        shutil.copyfile(self.source/'bad_gem.png',self.stage/'gem15_common.png')
        with self.assertRaises(ValueError):pp.apply(self.stage,POLICY,['gem15_common'],self.root)
        self.assertFalse((self.dest/'gem15_common.png').exists())

    def test_apply_rejects_untracked_png_and_unknown_allow(self):
        self.pulled()
        with self.assertRaises(ValueError):pp.apply(self.stage,POLICY,['typo'],self.root)
        shutil.copyfile(self.source/'clean_gem.png',self.stage/'extra.png')
        with self.assertRaises(ValueError):pp.apply(self.stage,POLICY,root=self.root)

    def test_apply_refuses_invalid_png_even_with_allow(self):
        report=self.pulled();path=self.stage/'gem15_common.png';path.write_text('not png')
        report['records'][0]['sha256']=pp.sha(path);pp.write_json(self.stage/'stage.json',report)
        with self.assertRaises(ValueError):pp.apply(self.stage,POLICY,['gem15_common'],self.root)

    def test_apply_copy_failure_rolls_back_previous_pngs(self):
        entries=[{'name':'rcui__gem15_'+suffix,'media_id':ID1,'created_at':'2026-01-01T00:00:00Z','path':'clean_gem.png'} for suffix in ('common','rare')]
        pp.pull(self.stage,self.fixture(entries),root=self.root)
        for suffix in ('common','rare'):shutil.copyfile(self.source/'bad_gem.png',self.dest/('gem15_'+suffix+'.png'))
        previous={p.name:pp.sha(p) for p in self.dest.glob('*.png')}
        original=pp.shutil.copyfile
        def copy(source,target,*args,**kwargs):
            if Path(source)==self.stage/'gem15_rare.png':raise OSError('injected second copy failure')
            return original(source,target,*args,**kwargs)
        with patch.object(pp.shutil,'copyfile',side_effect=copy),self.assertRaises(OSError):
            pp.apply(self.stage,POLICY,root=self.root)
        self.assertEqual({p.name:pp.sha(p) for p in self.dest.glob('*.png')},previous)
        receipt=next((self.root/'production/ui_design/receipts').glob('*.json'))
        self.assertEqual(json.loads(receipt.read_text())['status'],'rolled_back')

    def test_apply_import_sidecar_is_reported_but_unchanged(self):
        self.pulled()
        sidecar=self.dest/'gem15_common.png.import';sidecar.write_text('[params]\nmipmaps/generate=true\ncompress/mode=2\n')
        before=sidecar.read_bytes()
        result=pp.apply(self.stage,POLICY,root=self.root)
        self.assertEqual(result['files'][0]['import_settings']['status'],'inconsistent')
        self.assertEqual(sidecar.read_bytes(),before)

    def test_apply_rejects_external_import_sidecar(self):
        self.pulled()
        (self.dest/'gem15_common.png.import').symlink_to('/etc/passwd')
        with self.assertRaises(ValueError):pp.apply(self.stage,POLICY,root=self.root)
        self.assertFalse((self.dest/'gem15_common.png').exists())

    def test_import_settings_consistent_and_inconsistent(self):
        path=self.dest/'x.png';sidecar=Path(str(path)+'.import')
        good='[remap]\nimporter="texture"\n[params]\nmipmaps/generate=false\ncompress/mode=0\n'
        sidecar.write_text(good)
        self.assertEqual(pp.import_status(path)['status'],'consistent')
        sidecar.write_text(good.replace('generate=false','generate=true'))
        self.assertEqual(pp.import_status(path)['status'],'inconsistent')
        self.assertIn('true',sidecar.read_text())

    def test_output_symlink_escape(self):
        (self.root/'tests/artifacts').mkdir(parents=True)
        (self.root/'tests/artifacts/escape').symlink_to(ROOT.parent, target_is_directory=True)
        with self.assertRaises(ValueError):pp.artifact(self.root/'tests/artifacts/escape',self.root)

    def test_audit_json_and_native_4x_contact_sheet(self):
        self.stage.mkdir(parents=True)
        shutil.copyfile(self.source/'bad_gem.png',self.stage/'gem15_common.png')
        report=pp.audit_directory(self.stage,POLICY,root=self.root)
        summary=pp.save_audit(report,self.stage,self.out,self.root)
        self.assertEqual(summary,report['summary'])
        self.assertEqual(summary['flagged'],1)
        with Image.open(self.out/'contact.png') as sheet:
            self.assertGreaterEqual(sheet.width,128)
            self.assertEqual(sheet.height,228)
        self.assertIn('gem15_common',(self.out/'summary.txt').read_text())

    def test_policy_runtime_nine_patch_margins(self):
        self.assertEqual(pp.policy_for('panel13_thin',POLICY)['nine_patch'],[24]*4)
        self.assertEqual(pp.policy_for('btn13_stone_normal',POLICY)['nine_patch'],[14]*4)
        self.assertEqual(pp.policy_for('slot5_selected',POLICY)['nine_patch'],[12]*4)
        self.assertNotIn('design_size',pp.policy_for('rune_fire_g1',POLICY))
        self.assertEqual(pp.policy_for('icon_close',POLICY)['design_size'],[48,48])



@unittest.skipUnless(shutil.which('node'), 'Node is needed only for the plugin mock')
class ExportScriptTests(unittest.TestCase):
    def run_export(self, boards=None, options=None, fail_upload=False):
        payload = {'script': (ROOT/'production/ui_design/penpot_export_all.js').read_text(),
                   'boards': boards if boards is not None else [self.board('gem15_common')],
                   'options': options or {}, 'fail_upload': fail_upload}
        harness = r"""
const fs = require('fs');
const payload = JSON.parse(fs.readFileSync(0, 'utf8'));
const calls = [];
function hydrate(s) {
  s.children = (s.children || []).map(hydrate);
  s.export = async config => { calls.push({op:'export',name:s.name,config}); return new Uint8Array([1,2,3]); };
  return s;
}
const boards = payload.boards.map(hydrate);
const page = {id:'page1',name:'Test',findShapes: criteria => {calls.push({op:'find',criteria});return boards;}};
const penpot = {currentFile:{pages:[page]},currentPage:page,uploadMediaData: async (name, bytes, mime) => {
 calls.push({op:'upload',name,length:bytes.length,mime});
 if(payload.fail_upload) throw new Error('upload failed');return {id:'media1'};
}};
const storage = {penpotExportOptions:payload.options};
const AsyncFunction = Object.getPrototypeOf(async function(){}).constructor;
(async () => {
 try { const result = await new AsyncFunction('penpot','storage',payload.script)(penpot,storage);process.stdout.write(JSON.stringify({result,calls})); }
 catch(error) { process.stdout.write(JSON.stringify({error:String(error),calls})); }
})();
"""
        result=pp.subprocess.run(['node','-e',harness],input=json.dumps(payload),text=True,capture_output=True,timeout=10,check=True)
        return json.loads(result.stdout)

    def board(self,name,children=None):
        return {'id':name,'name':'rcui / '+name,'type':'board','clipContent':True,
                'bounds':{'x':100,'y':200,'width':16,'height':16},'width':16,'height':16,'children':children or []}

    def test_plugin_exports_png_scale2_and_uploads_correct_media(self):
        result=self.run_export()
        self.assertEqual(result['result']['errors'],[])
        self.assertEqual(result['result']['exports'][0]['expected_size'],[32,32])
        self.assertEqual(next(c for c in result['calls'] if c['op']=='export')['config'],{'type':'png','scale':2})
        self.assertEqual(next(c for c in result['calls'] if c['op']=='upload')['name'],'rcui__gem15_common')

    def test_plugin_warns_large_copied_group_outside_board_clip(self):
        group={'id':'g','name':'copied card group','type':'group','bounds':{'x':90,'y':190,'width':80,'height':80}}
        result=self.run_export([self.board('gem15_common',[group])])
        warning=result['result']['warnings'][0]
        self.assertEqual(warning['code'],'outside_clip')
        self.assertEqual(warning['clip_ancestors'],['gem15_common'])

    def test_plugin_detects_nested_clipping_even_inside_export_board(self):
        child={'id':'inner','name':'overflows small board','type':'rectangle','bounds':{'x':105,'y':205,'width':8,'height':8}}
        nested={'id':'clip','name':'small','type':'board','clipContent':True,'bounds':{'x':103,'y':203,'width':5,'height':5},'children':[child]}
        result=self.run_export([self.board('gem15_common',[nested])])
        self.assertIn('clip',result['result']['warnings'][0]['clip_ancestors'])

    def test_plugin_duplicate_names_fail_before_any_export(self):
        result=self.run_export([self.board('x'),self.board('x')])
        self.assertIn('error',result)
        self.assertFalse(any(c['op']=='upload' for c in result['calls']))

    def test_plugin_missing_requested_name_fails_before_export(self):
        result=self.run_export(options={'names':['missing']})
        self.assertIn('error',result)
        self.assertFalse(any(c['op']=='export' for c in result['calls']))

    def test_plugin_name_and_page_selection(self):
        result=self.run_export([self.board('one'),self.board('two')],{'names':['rcui / two'],'page':'Test'})
        self.assertEqual([r['name'] for r in result['result']['exports']],['two'])

    def test_plugin_hidden_children_are_ignored(self):
        group={'id':'g','name':'hidden','hidden':True,'type':'group','bounds':{'x':0,'y':0,'width':500,'height':500}}
        self.assertEqual(self.run_export([self.board('one',[group])])['result']['warnings'],[])

    def test_plugin_upload_failure_is_reported_per_board(self):
        result=self.run_export(fail_upload=True)['result']
        self.assertEqual(result['exports'],[])
        self.assertEqual(len(result['errors']),1)


if __name__ == '__main__':
    unittest.main()
