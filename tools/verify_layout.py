#!/usr/bin/env python3
"""Validate the deliverable without an old project, archive or external account."""
from pathlib import Path
import hashlib
import json
import re
import sys

ROOT = Path(__file__).resolve().parents[1]


def main():
    errors = []
    def live(p):        # work/<task>/ holds disposable agent copies of the whole game while a task runs
        return 'node_modules' not in p.parts and p.relative_to(ROOT).parts[0] not in ('work', '_build')
    projects = [p.relative_to(ROOT).as_posix() for p in ROOT.rglob('project.godot') if live(p)]
    # Nested projects the game never loads (Godot skips a folder holding its own project.godot): the documented
    # export include-filter probe, and untouched upstream projects inside .gdignore'd source folders (VFX packs).
    def nested_ok(rel):
        parts = Path(rel).parts[:-1]
        if rel in ('tools/export_filter_probe/project.godot',):
            return True
        return any((ROOT.joinpath(*parts[:i]) / '.gdignore').is_file() for i in range(1, len(parts) + 1))
    if 'project.godot' not in projects or any(p != 'project.godot' and not nested_ok(p) for p in projects):
        errors.append({'projects': projects})
    for folder in ['production', 'docs', 'rules', 'work', 'assets', 'fonts', '_build', 'tests/artifacts']:
        if not (ROOT/folder/'.gdignore').is_file():
            errors.append('Missing .gdignore: '+folder)
    for old in ['archive', 'asset-work', 'release', 'scenes', 'ui_design', 'mvp']:
        if (ROOT/old).exists():
            errors.append('Obsolete root folder: '+old)
    work = ROOT/'work'
    active_tasks = sorted(p.name for p in work.iterdir() if p.is_dir()) if work.is_dir() else []
    manifest = json.loads((ROOT/'production/specs/asset_manifest.json').read_text())
    for entry in manifest['assets']:
        p = ROOT/entry['path']
        if not p.is_file() or hashlib.sha256(p.read_bytes()).hexdigest() != entry['sha256']:
            errors.append('Asset manifest mismatch: '+entry['path'])
    tower = ROOT/'production/vox/user/standartTower.vox'
    final = ROOT/'production/vox/final/standartTower.vox'
    for source in [tower, final]:
        if not source.is_file():
            errors.append('Missing approved tower source: '+source.relative_to(ROOT).as_posix())
    if tower.is_file() and final.is_file() and tower.read_bytes() != final.read_bytes():
        errors.append('Approved tower differs from user source')
    specs = [p.relative_to(ROOT).as_posix() for p in ROOT.rglob('rune_mechanics_v1.json') if live(p)]
    if specs != ['data/rune_mechanics_v1.json']:
        errors.append({'mechanics_specs': specs})
    sys.path.insert(0, str(ROOT/'rules/python'))
    import resolver
    if resolver.SPEC_PATH != ROOT/'data/rune_mechanics_v1.json':
        errors.append('Python is not reading the game spec')
    missing = []
    for base in ['scripts', 'ui', 'shaders', 'tests', 'tools']:
        for p in (ROOT/base).rglob('*'):
            if p.suffix not in {'.gd', '.tscn', '.tres', '.gdshader'} or 'artifacts' in p.relative_to(ROOT).parts:
                continue   # tests/artifacts holds dated before/after snapshots of old files, not live code
            for ref in re.findall(r'["\']res://([^"\'\s]+)["\']', p.read_text()):
                if any(token in ref for token in ['%', '{', '+']) or ref.startswith('tests/artifacts/'):
                    continue
                if not (ROOT/ref).exists():
                    missing.append({'file': p.relative_to(ROOT).as_posix(), 'reference': ref})
    if missing:
        errors.append({'missing_res_references': missing})
    if not (ROOT/'production/skills/rune-voxel-factory/SKILL.md').is_file():
        errors.append('Missing canonical skill: production/skills/rune-voxel-factory/SKILL.md')
    for client in ['.claude', '.cursor']:
        p = ROOT/client/'skills/rune-voxel-factory/SKILL.md'
        if p.resolve() != ROOT/'production/skills/rune-voxel-factory/SKILL.md':
            errors.append('Broken skill link: '+client)
    for config in ['.mcp.json', 'opencode.json', '.cursor/mcp.json']:
        if (ROOT/config).exists():
            text = (ROOT/config).read_text()
            if 'asset-work/' in text or 'project-TD.new' in text:
                errors.append('Obsolete config path: '+config)
    # paths of the pre-2026-11-02 layout must not survive in live code, tests, tools, rules or current docs
    # (docs/research and docs/reports are dated historical records and keep their original paths)
    stale = []
    pat = re.compile(r'asset-work/|claude-tileset|project-TD\.new|codex-mvp|/mvp/')
    for base in ['scripts', 'ui', 'shaders', 'tests', 'tools', 'rules', 'data', 'production/ui_design', 'production/specs']:
        for p in (ROOT/base).rglob('*'):
            if not p.is_file() or p.suffix not in {'.gd', '.tscn', '.tres', '.gdshader', '.py', '.sh', '.json', '.md', '.js'}:
                continue
            if 'artifacts' in p.parts or p == Path(__file__).resolve():
                continue
            for i, line in enumerate(p.read_text(errors='ignore').splitlines(), 1):
                if pat.search(line):
                    stale.append(f'{p.relative_to(ROOT).as_posix()}:{i}')
    for doc in ['AGENTS.md', 'CLAUDE.md', 'README.md', 'docs/PROJECT_OVERVIEW.md', 'docs/DECISIONS.md', 'docs/RUNE_MECHANICS.md', 'docs/SANDBOX.md', 'docs/PERF.md', 'docs/ASSET_WORKFLOW.md']:
        for i, line in enumerate((ROOT/doc).read_text().splitlines(), 1):
            if pat.search(line):
                stale.append(f'{doc}:{i}')
    if stale:
        errors.append({'stale_old_layout_paths': stale})
    result = {'ok': not errors, 'active_work_tasks': active_tasks, 'godot_projects': projects, 'mechanics_spec': specs,
              'approved_assets_checked': len(manifest['assets']), 'errors': errors}
    out = ROOT/'tests/artifacts/layout.json'
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(result, indent=2)+'\n')
    print(json.dumps(result, indent=2))
    return 0 if result['ok'] else 1


if __name__ == '__main__':
    sys.exit(main())
