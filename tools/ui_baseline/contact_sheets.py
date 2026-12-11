#!/usr/bin/env python3
"""Build and verify the immutable BASELINE-001 capture set."""

import argparse
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import time

from PIL import Image, ImageDraw, ImageFont


TOOL = Path(__file__).resolve().parent
PROJECT = TOOL.parent.parent
BASELINE = PROJECT / "tests/artifacts/factory2d/baseline"
DOCS = PROJECT / "docs/asset_factory"
MASTER = "1920x1080"
RESOLUTIONS = ("1280x720", "2560x1440", "3840x2160", "3440x1440", "1920x1200")
SCALE_RESOLUTIONS = (MASTER, RESOLUTIONS[0])
SCALES = ("0.75", "0.85", "1.0", "1.25", "1.5")
SHEETS = ("CONTACT_SHEET_1080P.png", "CONTACT_SHEET_RESOLUTIONS.png", "CONTACT_SHEET_SCALES.png")
MARKER_START = "<!-- BASELINE-COVERAGE-START -->"
MARKER_END = "<!-- BASELINE-COVERAGE-END -->"


def inventory():
    # The ordered literal shot declarations are the executable coverage inventory.
    source = (TOOL / "capture.gd").read_text()
    states = re.findall(r'await shot\("([a-z0-9_]+)", "([a-z0-9_]+)"', source)
    if len(states) != len(set(states)) or not states:
        raise ValueError("Missing or duplicate capture declarations")
    screens = defaultdict(list)
    for screen, state in states:
        screens[screen].append(state)
    overrides = dict(re.findall(r'"([a-z0-9_]+)": "([a-z0-9_]+)"',
                                source.split("const REPRESENTATIVES := {", 1)[1].split("}", 1)[0]))
    representatives = {screen: overrides.get(screen, variants[0]) for screen, variants in screens.items()}
    scale_screens = re.findall(r'"([a-z0-9_]+)"',
                               source.split("const SCALE_SCREENS := [", 1)[1].split("]", 1)[0])
    assert len(scale_screens) == len(set(scale_screens)) == 8
    assert set(overrides) <= set(screens)
    assert all(state in screens[screen] for screen, state in representatives.items())
    assert set(scale_screens) <= set(screens)
    return screens, representatives, scale_screens


def matrix():
    yield MASTER, "1.0", "en", "full"
    yield MASTER, "1.0", "tr", "full"
    for resolution in RESOLUTIONS:
        yield resolution, "1.0", "en", "representative"
    for resolution in SCALE_RESOLUTIONS:
        for scale in SCALES:
            if scale != "1.0":  # The unmodified reference is shared with A or B.
                yield resolution, scale, "en", "scale"


def expected_for(mode):
    screens, representatives, scale_screens = inventory()
    if mode == "full":
        return {(screen, state) for screen, states in screens.items() for state in states}
    return {(screen, state) for screen, state in representatives.items()
            if mode == "representative" or screen in scale_screens}


def json_lines(path):
    with path.open() as stream:
        return [json.loads(line) for line in stream]


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def write_json(path, data):
    temp = path.with_name(path.name + ".pending")
    temp.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
    temp.replace(path)


def read_case(path, size, scale, lang, mode, verify_images=False):
    records = {}
    expected = expected_for(mode)
    dimensions = tuple(map(int, size.split("x")))
    for row in json_lines(path / "captures.jsonl"):
        key = row["screen"], row["state"]
        filename = f"{key[0]}__{key[1]}.png"
        if key not in expected or key in records or row["file"] != filename:
            raise ValueError(f"Unexpected or duplicate capture in {path}: {key}")
        scale_kind = "emulated scale" if mode == "scale" else "native"
        if (row["resolution"], row["scale"], row["lang"], row["scale_kind"]) != (size, float(scale), lang, scale_kind):
            raise ValueError(f"Capture metadata disagrees with the matrix: {path / filename}")
        if not row["controls"] or not row["source_scripts"] or row.get("fixture_validation"):
            raise ValueError(f"Capture has incomplete layout evidence: {path / filename}")
        for source in row["source_scripts"]:
            if not (PROJECT / source).is_file():
                raise ValueError(f"Missing source reference: {source}")
        with Image.open(path / filename) as image:
            if image.size != dimensions or image.format != "PNG":
                raise ValueError(f"Unexpected image size or format: {path / filename}")
            if verify_images:
                image.verify()
        if verify_images:
            with Image.open(path / filename) as image:
                if all(lo == hi for lo, hi in image.convert("RGB").getextrema()):
                    raise ValueError(f"Uniform framebuffer: {path / filename}")
        records[key] = row
    if set(records) != expected or {item.name for item in path.glob("*.png")} != {r["file"] for r in records.values()}:
        raise ValueError(f"Capture set disagrees with the matrix in {path}. Missing: {sorted(expected - set(records))}")
    return records


def case_path(size, scale, lang):
    return BASELINE / size / scale / lang


def case_check(args):
    records = read_case(Path(args[0]), *args[1:], verify_images=True)
    print(f"{len(records)} PNGs and layout rows verified")


def fingerprint():
    tracked = subprocess.check_output(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard",
         "--", "assets", "data", "fonts", "scripts", "shaders", "ui", "production/specs",
         "vfx_packs", "project.godot", "main.tscn", "tools/ui_baseline"],
        cwd=PROJECT,
    ).decode().split("\0")
    combined = hashlib.sha256()
    count = 0
    for name in sorted(set(tracked) - {""}):
        path = PROJECT / name
        if path.suffix == ".uid":
            continue
        value = digest(path) if path.is_file() else "deleted"
        combined.update(f"{name}\0{value}\n".encode())
        count += 1
    return {"git_head": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=PROJECT).decode().strip(),
            "runtime_and_tool_files": count, "runtime_and_tool_sha256": combined.hexdigest()}


def provenance(version):
    snapshot = fingerprint()
    snapshot["godot_version"] = version
    snapshot["git_dirty"] = bool(subprocess.check_output(
        ["git", "status", "--porcelain", "--untracked-files=normal"], cwd=PROJECT))
    path = BASELINE / "provenance.json"
    if path.exists():
        old = json.loads(path.read_text())
        if any(snapshot[k] != old[k] for k in snapshot if k != "git_dirty"):
            raise ValueError("Source or Godot version changed since this baseline was started. Preserve this set and use a clean output directory.")
    else:
        write_json(path, snapshot)


def record(args):
    size, scale, lang, mode, code, duration, log, xdg, *command = args
    row = {
        "resolution": size, "scale": scale, "lang": lang, "mode": mode,
        "exit_code": int(code), "elapsed_seconds": float(duration), "log": log,
        "environment_directory": xdg,
        "cwd": ".", "argv": command, "command": shlex.join(command),
    }
    with (BASELINE / "run_commands.jsonl").open("a") as output:
        output.write(json.dumps(row, ensure_ascii=False) + "\n")


def all_captures():
    results = {}
    for size, scale, lang, mode in matrix():
        folder = case_path(size, scale, lang)
        records = read_case(folder, size, scale, lang, mode)
        for key, row in records.items():
            results[size, scale, lang, *key] = folder / row["file"]
    return results


def label_font():
    project_font = next(iter(sorted((PROJECT / "fonts").rglob("*.ttf"))), None)
    if project_font:
        return ImageFont.truetype(str(project_font), 19)
    return ImageFont.load_default(size=19)


def build_sheet(destination, title, items, columns, tile_width, pixel_height):
    label_height = 34
    title_height = 52
    tile_height = pixel_height + label_height
    rows = (len(items) + columns - 1) // columns
    with Image.new("RGB", (columns * tile_width, title_height + rows * tile_height), "#141720") as sheet:
        draw = ImageDraw.Draw(sheet)
        font = label_font()
        draw.text((12, 14), title, font=font, fill="#f2d898")
        for index, (path, label) in enumerate(items):
            left = index % columns * tile_width
            top = title_height + index // columns * tile_height
            draw.text((left + 8, top + 6), label, font=font, fill="#f1f1f1")
            with Image.open(path) as original:
                original.thumbnail((tile_width, pixel_height), Image.Resampling.LANCZOS)
                x = left + (tile_width - original.width) // 2
                y = top + label_height + (pixel_height - original.height) // 2
                sheet.paste(original, (x, y))
        sheet.save(destination, format="PNG", compress_level=3)


def sheets(captures):
    screens, representatives, scale_screens = inventory()
    full = []
    for screen, states in screens.items():
        for state in states:
            for lang in ("en", "tr"):
                full.append((captures[MASTER, "1.0", lang, screen, state],
                             f"{lang.upper()}  |  {screen} / {state}"))
    resolutions = [
        (captures[size, "1.0", "en", screen, state], f"{size}  |  {screen} / {state}")
        for screen, state in representatives.items() for size in (MASTER, *RESOLUTIONS)
    ]
    scales = [
        (captures[size, scale, "en", screen, representatives[screen]],
         f"{size}  |  {scale} emulated scale  |  {screen}" + (" (native reference)" if scale == "1.0" else ""))
        for screen in scale_screens for size in SCALE_RESOLUTIONS for scale in SCALES
    ]
    for name, title, items, columns, width, height in [
        (SHEETS[0], "1920x1080  |  Native 1.0  |  EN + TR", full, 8, 960, 540),
        (SHEETS[1], "Resolution matrix  |  Native 1.0  |  EN", resolutions, 6, 600, 360),
        (SHEETS[2], "Emulated scale sweep  |  1920x1080 + 1280x720  |  EN", scales, 5, 600, 338),
    ]:
        path = BASELINE / name
        temp = path.with_suffix(".pending")
        build_sheet(temp, title, items, columns, width, height)
        temp.replace(path)


def coverage():
    document = DOCS / "VISUAL_BASELINE.md"
    if not document.is_file():
        return
    source = document.read_text()
    before, rest = source.split(MARKER_START, 1)
    _, after = rest.split(MARKER_END, 1)
    screens, representatives, scale_screens = inventory()
    accepted = set()
    for size, scale, lang, mode in matrix():
        path = case_path(size, scale, lang)
        if path.is_dir():
            accepted.update((size, scale, lang, *key) for key in read_case(path, size, scale, lang, mode))
    planned = sum(len(expected_for(mode)) for _, _, _, mode in matrix())
    current = f"**Rendered coverage** {len(accepted)}/{planned} unique PNGs."
    if not accepted:
        current += " No rendered slice has been accepted. See the run evidence below."
    lines = ["", "", current, "",
             "| Screen | State | A EN | A TR | B EN | C EN, emulated scale |",
             "|---|---|---|---|---|---|"]
    for screen, states in screens.items():
        for state in states:
            en, tr = ["Yes" if (MASTER, "1.0", lang, screen, state) in accepted else "No" for lang in ("en", "tr")]
            representative = representatives[screen] == state
            b_count = sum((size, "1.0", "en", screen, state) in accepted for size in RESOLUTIONS)
            c_count = sum((size, scale, "en", screen, state) in accepted
                          for size in SCALE_RESOLUTIONS for scale in SCALES)
            b = f"{b_count}/5" if representative else "—"
            c = f"{c_count}/10" if representative and screen in scale_screens else "—"
            lines.append(f"| {screen} | {state} | {en} | {tr} | {b} | {c} |")
    lines.extend(("", ""))
    document.write_text(before + MARKER_START + "\n".join(lines) + MARKER_END + after)


def finalize():
    start = time.monotonic()
    snapshot = json.loads((BASELINE / "provenance.json").read_text())
    for key, value in fingerprint().items():
        if snapshot[key] != value:
            raise ValueError("Source changed during capture")
    captures = all_captures()
    sheets(captures)
    published = DOCS / "baseline"
    published.mkdir(exist_ok=True)
    for name in SHEETS:
        shutil.copyfile(BASELINE / name, published / name)
        if digest(BASELINE / name) != digest(published / name):
            raise ValueError(f"Documentation sheet copy mismatch: {name}")
    commands = json_lines(BASELINE / "run_commands.jsonl")
    files = {str(path.relative_to(BASELINE)): digest(path) for path in sorted(BASELINE.rglob("*"))
             if path.is_file() and path.name != "manifest.json"}
    coverage()
    write_json(BASELINE / "manifest.json", {
        "schema_version": 1, **snapshot, "seed": 42, "fixed_fps": 60,
        "captures": len(captures), "run_commands": commands,
        "contact_sheet_seconds": round(time.monotonic() - start, 3), "sha256": files,
    })


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("action", choices=["plan", "stats", "check", "record", "provenance", "coverage", "finalize"])
    cli.add_argument("args", nargs=argparse.REMAINDER)
    options = cli.parse_args()
    match options.action:
        case "plan":
            for row in matrix():
                print(*row, sep="\t")
        case "stats":
            screens, representatives, scale_screens = inventory()
            print(f"{len(screens)} screens, {len(expected_for('full'))} states per language, "
                  f"{len(representatives)} resolution representatives, {len(scale_screens)} emulated scale representatives")
            print(f"{len(list(matrix()))} runs, {sum(len(expected_for(mode)) for _, _, _, mode in matrix())} unique PNGs")
        case "check":
            case_check(options.args)
        case "record":
            record(options.args)
        case "provenance":
            provenance(options.args[0])
        case "coverage":
            coverage()
        case "finalize":
            finalize()


if __name__ == "__main__":
    main()
