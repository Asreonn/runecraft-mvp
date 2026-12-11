#!/usr/bin/env python3
"""Collect measured facts for review gate 1 into docs/asset_factory/data/gate1_status.json (sheet section 12 + HTML).

Only reads real outputs; anything missing is reported as "pending", never invented:
  - factory bench:      tests/artifacts/factory2d/bench.json            (factory2d bench --json)
  - factory tests:      tests/artifacts/factory2d/test_summary.json      ({"ran": N, "failures": F, "errors": E, "skipped": S})
  - schema suite:       tests/artifacts/factory2d/schema_suite.json      (JSON-Schema-Test-Suite pass counts)
  - baseline manifest:  tests/artifacts/factory2d/baseline/manifest.json
  - agent usage:        docs/asset_factory/reports/agents/AGENT_USAGE.json
  - dependency choices: docs/asset_factory/data/dependency_decisions.json
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
ART = ROOT / "tests" / "artifacts" / "factory2d"


def load(p: Path):
    try:
        return json.loads(p.read_text())
    except Exception:
        return None


def main():
    lines = []
    head = lambda s: lines.append(["head", s])  # noqa: E731
    head("Factory core (Codex C1, FACTORY-CORE-001)")
    tests = load(ART / "test_summary.json")
    if tests:
        bad = tests.get("failures", 0) + tests.get("errors", 0)
        lines.append(["ok" if bad == 0 else "bad", f"factory unit tests: {tests['ran'] - bad}/{tests['ran']} passed, {tests.get('skipped', 0)} skipped"])
    else:
        lines.append(["warn", "factory unit tests: pending"])
    suite = load(ART / "schema_suite.json")
    if suite:
        lines.append(["ok" if suite.get("failed", 0) == 0 else "warn",
                      f"JSON-Schema-Test-Suite (draft 2020-12, supported keywords): {suite.get('passed')}/{suite.get('total')} passed, "
                      f"{suite.get('skipped_files', suite.get('skipped', 0))} unsupported skipped"])
    else:
        lines.append(["warn", "JSON-Schema-Test-Suite run: pending"])
    head("Measured performance (cold / warm, ms)")
    bench = load(ART / "bench.json")
    if bench:
        targets = {"validate": 100, "icon": 200, "primitive": 200, "compile": 500, "component_preview": 1000}
        for k, v in bench.get("results", bench).items():
            if not isinstance(v, dict):
                continue
            cold, warm = v.get("cold_ms"), v.get("warm_ms")
            tgt = next((t for key, t in targets.items() if key in k), None)
            ok = tgt is None or (warm is not None and warm <= tgt)
            lines.append(["ok" if ok else "warn", f"{k}: cold {cold} · warm {warm}" + (f" (target {tgt})" if tgt else "")])
    else:
        lines.append(["warn", "factory2d bench: pending"])
    meta = load(ROOT / "docs/asset_factory/review/01_design_system/sheet_meta.json")
    if meta:
        lines.append(["ok", f"this sheet: tokens {meta['resolve_ms']} ms, SVG build {meta['svg_build_ms']} ms, resvg 7680 px render {meta['resvg_render_ms']} ms"])
    head("Visual baseline (GPU, real renderer)")
    man = load(ART / "baseline" / "manifest.json")
    if man:
        files = man.get("files", man.get("images", []))
        lines.append(["ok", f"baseline: {len(files)} PNGs, sha256 manifest, read-only ({man.get('godot', man.get('godot_version', ''))})"])
    else:
        lines.append(["warn", "baseline: capture running / pending (tools/ui_baseline/run.sh)"])
    head("Open-source decisions (license-checked)")
    dec = load(ROOT / "docs/asset_factory/data/dependency_decisions.json")
    if dec:
        for d in dec:
            lines.append(["ok" if d["decision"] in ("adopt", "adapt") else "info", f"{d['decision'].upper()} {d['name']} ({d['license']}): {d['use']}"])
    else:
        lines.append(["warn", "dependency decisions: pending"])
    head("Agents (provider-reported usage)")
    use = load(ROOT / "docs/asset_factory/reports/agents/AGENT_USAGE.json")
    if use:
        for u in use.get("codex", []):
            if u.get("status") == "ok":
                lines.append(["info", f"{u['label']}: input {u['input_tokens']:,} (cached {u['cache_hit_ratio'] * 100:.1f} %), output {u['output_tokens']:,}"])
            else:
                lines.append(["warn", f"{u['label']}: usage unavailable ({u.get('reason')})"])
    else:
        lines.append(["warn", "agent usage: pending"])
    out = ROOT / "docs/asset_factory/data/gate1_status.json"
    out.write_text(json.dumps({"lines": lines}, indent=1, ensure_ascii=False))
    print(f"{len(lines)} status lines -> {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
