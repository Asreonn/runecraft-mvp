"""Render the Batch E factory screens and compare them with Claude's concepts."""
from argparse import ArgumentParser
import importlib.util
import sys

from .core.errors import ARTIFACTS, ROOT, write_json
from .core.service import Service
from .preview_batch_d import compare, render

REVIEW = ROOT / "docs/asset_factory/review"
CONCEPTS = REVIEW / "00_directions/screens_E"
OUTPUT = REVIEW / "02_components/batch_e"
SCREENS = {
    name: "screen.preview.f_" + name.lower()
    for name in (
        "RUN_END_DEFEAT", "RUN_END_VICTORY", "ARTIFACT_PICK", "ARTIFACT_REPLACE",
        "MAIN_MENU", "MAIN_MENU_ACCOUNT", "RITUAL_EXPANDED",
    )
}


def rebuild_concepts():
    for directory in ("work_ref/f2d_directions", "work/f2d_directions"):
        source = ROOT / directory / "screens_e.py"
        if source.is_file():
            break
    else:
        raise FileNotFoundError("Claude's staged screens_e.py is needed to rebuild the concepts")
    spec = importlib.util.spec_from_file_location("screens_e", source)
    module = importlib.util.module_from_spec(spec)
    previous_path, previous_args = sys.path[:], sys.argv
    try:
        spec.loader.exec_module(module)
        module.OUT = ARTIFACTS / "batch_e_concepts"
        sys.argv = [str(source)]
        module.main()
        return module.OUT
    finally:
        sys.path[:] = previous_path
        sys.argv = previous_args


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--rebuild-concepts", action="store_true")
    args = parser.parse_args()
    concepts = rebuild_concepts() if args.rebuild_concepts else CONCEPTS
    service = Service()
    service.refresh()
    service.fonts.refresh()
    results = {}
    for name, asset in SCREENS.items():
        directory = OUTPUT / name
        result = compare(directory, "", concepts / f"{name}.png", render(service, asset))
        result["mean_absolute_rgb"] = sum(result["mean_absolute_rgb_error"]) / 3
        write_json(directory / "comparison.json", result)
        results[name] = result
    write_json(OUTPUT / "comparison.json", results)


if __name__ == "__main__":
    main()
